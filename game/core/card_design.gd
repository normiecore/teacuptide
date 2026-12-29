class_name CardDesign
extends RefCounted
## A card of the player's own, as data: which paper it is on and what lies on it, the lowest first. Kept with its picture on
## the phone (play/pictures.gd) and drawn by ui/postcard.gd. A place on it is in the card's own units, 360 by 480.
##
## {v, paper, then, items: [...]}, where `then` shows how the place was found above how it is, and an item is one of
##   {k: "words", text, hand, ink, at: [x, y], turn, size}, with `auto` while the game keeps it where the paper has room for it
##   {k: "sticker", id, at, turn, size}, whose id says what it is a picture of (play/stickers.gd)
##   {k: "shape", id, ink, at, turn, size}, cut out of paper
##   {k: "line", ink, wide, points: [x, y, x, y, ...]}, drawn by a finger
## Ids that have shipped are never renamed. What a newer build wrote is kept, and only not drawn.

const V := 1
const SIZE := Vector2(360, 480)
const PAPERS := ["instant", "full", "kraft", "plain", "waves", "rope", "shells", "stars", "ferns", "ice"]
const HANDS := {"marker": "Caveat", "pencil": "PatrickHand", "crayon": "GochiHand", "book": "Alegreya"}
const SHAPES := ["tape", "heart", "star", "moon", "sun", "shell", "leaf", "wave"]
const INKS := ["1d3a52", "fffaf0", "c8452f", "e08a2c", "e8c04a", "4f8a4a", "2f8790", "7a4f8f"]
const WIDES := [2.5, 5.0, 11.0]
const LETTERS := 120
const LEAST := 0.35  ## Of the size a thing is put down at.
const LARGEST := 4.0
const MOST := 60  ## Things on one card,
const LINES := 150  ## lines drawn on it,
const POINTS := 240  ## and points in one of those.
const NEAR := 1.2  ## A point less than this far off the line between its neighbours is left out.
## Where the place and the day go by themselves: at, turn, size and ink.
const CAPTION := {
	"instant": [[180, 456], 0.0, 0.62, "1d3a52"],
	"full": [[180, 458], 0.0, 0.62, "fffaf0"],
	"kraft": [[180, 456], 0.0, 0.62, "4a3323"],
	"plain": [[180, 451], 0.0, 0.58, "1d3a52"],
	"waves": [[180, 451], 0.0, 0.58, "25407a"],
	"rope": [[180, 451], 0.0, 0.58, "1f4a55"],
	"shells": [[180, 451], 0.0, 0.58, "7a3b30"],
	"stars": [[180, 451], 0.0, 0.58, "fff4dc"],
	"ferns": [[180, 451], 0.0, 0.58, "234a31"],
	"ice": [[180, 451], 0.0, 0.58, "2f5f78"],
}
const FIRST := Vector2(180, 425)  ## Where the first words go, between the picture and the day.


## A new one, with only where and when on it.
static func fresh(paper: String, under: String) -> Dictionary:
	var out := {"v": V, "paper": paper if paper in PAPERS else "instant", "then": false, "items": []}
	if under != "":
		out.items.append(words(under, "marker", INKS[0], SIZE * 0.5).merged({"auto": true}))
		_settle(out)
	return out


static func words(text: String, hand: String, ink: String, at: Vector2) -> Dictionary:
	return {"k": "words", "text": text.left(LETTERS), "hand": hand, "ink": ink, "at": [at.x, at.y], "turn": 0.0, "size": 1.0}


static func sticker(id: String, at: Vector2, turn := 0.0) -> Dictionary:
	return {"k": "sticker", "id": id, "at": [at.x, at.y], "turn": turn, "size": 1.0}


static func shape(id: String, ink: String, at: Vector2, turn := 0.0) -> Dictionary:
	return {"k": "shape", "id": id, "ink": ink, "at": [at.x, at.y], "turn": turn, "size": 1.0}


static func line(ink: String, wide: float) -> Dictionary:
	return {"k": "line", "ink": ink, "wide": wide, "points": []}


static func set_paper(design: Dictionary, paper: String) -> void:
	design.paper = paper
	_settle(design)


## The place and the day move to where this paper has room, for as long as nobody has moved them.
static func _settle(design: Dictionary) -> void:
	var to: Array = CAPTION[design.paper]
	for item: Dictionary in design.items:
		if item.k == "words" and item.has("auto"):
			item.merge({"at": to[0].duplicate(), "turn": to[1], "size": to[2], "ink": to[3]}, true)


## The player has moved it or written in it, so it stays as they have it.
static func own(item: Dictionary) -> void:
	item.erase("auto")


static func is_thing(item: Dictionary) -> bool:
	return item.k in ["words", "sticker", "shape"]


## Whether there is room for one more of a sort.
static func has_room(design: Dictionary, line_ := false) -> bool:
	var lines: int = design.items.filter(func(i: Dictionary) -> bool: return i.k == "line").size()
	return lines < LINES if line_ else design.items.size() - lines < MOST


static func at_of(item: Dictionary) -> Vector2:
	return Vector2(item.at[0], item.at[1])


## Never quite off the card, or it couldn't be had back.
static func put(item: Dictionary, at: Vector2) -> void:
	var on := at.clamp(Vector2(6, 6), SIZE - Vector2(6, 6))
	item.at = [snappedf(on.x, 0.1), snappedf(on.y, 0.1)]


static func points_of(item: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in item.points.size() / 2:
		out.append(Vector2(item.points[i * 2], item.points[i * 2 + 1]))
	return out


## A drawn line with only the points it needs.
static func simplify(points: PackedVector2Array) -> Array:
	var near := NEAR * 0.5
	var out := _thin(points, near)
	while out.size() > POINTS:
		near *= 1.6
		out = _thin(points, near)
	var flat := []
	for p in out:
		flat.append_array([snappedf(p.x, 0.1), snappedf(p.y, 0.1)])
	return flat


static func _thin(points: PackedVector2Array, near: float) -> PackedVector2Array:
	if points.size() < 3:
		return points
	var keep := {0: true, points.size() - 1: true}
	var parts := [[0, points.size() - 1]]
	while not parts.is_empty():
		var part: Array = parts.pop_back()
		var far := near
		var at := -1
		for i in range(part[0] + 1, part[1]):
			var gap := points[i].distance_to(Geometry2D.get_closest_point_to_segment(points[i], points[part[0]], points[part[1]]))
			if gap > far:
				far = gap
				at = i
		if at >= 0:
			keep[at] = true
			parts.append([part[0], at])
			parts.append([at, part[1]])
	var out := PackedVector2Array()
	for i in points.size():
		if keep.has(i):
			out.append(points[i])
	return out


## What was read from the phone, with whatever is wrong in it mended or left out. {} if it is no card at all.
static func tidy(from: Variant) -> Dictionary:
	if not from is Dictionary or not from.get("items") is Array:
		return {}
	var out: Dictionary = from.duplicate(true)
	out.v = int(from.v) if Mend.is_number(from.get("v")) else V
	out.paper = from.paper if from.get("paper") is String and from.paper in PAPERS else "plain"
	out.then = is_same(from.get("then"), true)
	out.items = []
	var things := 0
	var lines := 0
	for item: Variant in from.items:
		if not item is Dictionary or not item.get("k") is String:
			continue
		var kept: Dictionary = item.duplicate(true)
		if kept.k == "line":
			if lines < LINES and _tidy_line(kept):
				lines += 1
				out.items.append(kept)
		elif things < MOST and (not is_thing(kept) or _tidy_thing(kept)):
			things += 1
			out.items.append(kept)
	return out


static func _tidy_thing(item: Dictionary) -> bool:
	if not _is_place(item.get("at")):
		return false
	put(item, at_of(item))
	item.turn = wrapf(float(item.turn), -PI, PI) if Mend.is_number(item.get("turn")) else 0.0
	item.size = clampf(float(item.size), LEAST, LARGEST) if Mend.is_number(item.get("size")) else 1.0
	if item.k != "sticker":
		item.ink = _ink(item.get("ink"))
	if item.k == "words":
		item.text = item.text.left(LETTERS) if item.get("text") is String else ""
		item.hand = item.hand if item.get("hand") is String and HANDS.has(item.hand) else "marker"
		return item.text.strip_edges() != ""
	return item.get("id") is String and (item.k == "sticker" or item.id in SHAPES)


static func _tidy_line(item: Dictionary) -> bool:
	if not item.get("points") is Array or item.points.size() < 2 or not item.points.all(Mend.is_number):
		return false
	item.points = item.points.slice(0, mini(item.points.size() / 2, POINTS) * 2)
	item.ink = _ink(item.get("ink"))
	item.wide = clampf(float(item.wide), 1.0, 30.0) if Mend.is_number(item.get("wide")) else WIDES[1]
	return true


static func _ink(from: Variant) -> String:
	return from if from is String and Color.html_is_valid(from) else INKS[0]


static func _is_place(at: Variant) -> bool:
	return at is Array and at.size() == 2 and at.all(Mend.is_number)
