class_name Content
extends RefCounted
## Everything that can exist in the game, read from data/content.json. Numbers live there, not in code.

## Home tiles share one grid so a save only needs [x, y]. y grows towards the crab's face.
## These rectangles are permanent: saved homes refer to them.
const TERRACE_RECTS := {
	"terrace_1": Rect2i(0, 0, 6, 6),
	"terrace_2": Rect2i(0, -4, 7, 4),
	"terrace_3": Rect2i(-2, -10, 6, 6),
	"terrace_4": Rect2i(-3, -14, 12, 4),  # From here on, ground on a crab that has grown (core/grown.gd).
	"terrace_5": Rect2i(-7, -10, 5, 6),
	"terrace_6": Rect2i(7, -10, 5, 6),
	"terrace_7": Rect2i(9, -4, 4, 6),
	"terrace_8": Rect2i(-7, -4, 5, 4),
	"terrace_9": Rect2i(9, -14, 4, 4),  # And from here on, ground there is only on the larger shell (core/shell.gd).
	"terrace_10": Rect2i(-7, -14, 4, 4),
	"hill_1": Rect2i(-3, -18, 11, 4),  # Ground that only shells in data/shells.json have, each some of it. Behind,
	"hill_2": Rect2i(-3, -24, 8, 6),
	"hill_3": Rect2i(-3, -28, 5, 4),
	"hill_4": Rect2i(4, -10, 3, 1),  # what is bare shell between two gardens on the first two,
	"hill_5": Rect2i(8, 0, 1, 2),
	"hill_6": Rect2i(13, -12, 4, 10),  # and out to both sides, on the broad ones.
	"hill_7": Rect2i(12, -10, 1, 6),
	"hill_8": Rect2i(-11, -12, 4, 10),
}
const GARDEN := Rect2i(-11, -28, 28, 34)  ## Everything above, and what can be laid beside it. To look through when any tile will do.
## The floors inside the houses, on tiles no garden has. See core/rooms.gd. Kept apart, so that no friend's garden can have them.
const ROOM_RECTS := {"room_hut": Rect2i(20, 0, 4, 4), "room_cottage": Rect2i(28, 0, 6, 5), "room_loft": Rect2i(36, 0, 6, 5)}

## Where boards can be laid beside each terrace to make more of it: over the bulge of the shell, clear of the rod on the left
## and the ladder in front. What is laid there is part of that terrace (core/land.gd). These are permanent as well.
const LAND_RECTS := {
	"terrace_1": [Rect2i(-3, 0, 3, 3), Rect2i(6, 0, 2, 6)],
	"terrace_2": [Rect2i(-2, -4, 2, 4), Rect2i(7, -4, 2, 4)],
	"terrace_3": [Rect2i(4, -9, 3, 5)],
}
## What a thing is laid among. Things only get in the way of others in the same layer.
enum { SOLID, GROUND, LAND, RIM, SURFACE, HOUSE, WALL }

## Things for the home are kept a set to a file, data/home/SET.json, so that many can be worked on side by side. Each
## entry is written like one in content.json. What it may also say:
##   about    one line about it, for the satchel and for a touch that does nothing else
##   short    a shorter name for the cloth
##   turn     whose turn it is when several could be learnt, the lowest first and one at a time (core/unfold.gd)
##   day      the first day played on which it can be learnt (core/patterns.gd), with "after" for what comes before it
##   idea     what Nipper says when it has been learnt
##   try      {goal, say, stuck}: Nipper's idea once it stands in the garden, until it has been used
##   under    which of its cells can be walked under, counted along x first
##   joins    whether it is laid in rows, if its name says otherwise (core/groups.gd)
##   big      takes more than a visit to gather for
##   pocket   the pocket it is kept in, if that is not the one named after its file
const HOME_SETS := ["rest", "light", "kitchen", "dining", "craft", "garden", "ground", "play", "show", "indoors", "island", "workshop", "walls", "inner", "parlour", "yard", "glass", "finds", "bath", "boat", "inlay", "glow", "hung", "boxes", "lantern", "hamper", "dug", "ropes"]

var rules: Dictionary
var places := {}
var plants := {}
var objects := {}
var creatures := {}
var wonders := {}
var secrets := {}
var people := {}
var choices := {}
var terraces := {}
var sets := []  ## The pockets things to make are kept in: {id, name, picture, things}.
var outside := {}  ## One more, for what belongs in a garden. It is there only inside a house.
var inside := []  ## The pockets as they are inside a house: Indoors first, then what suits a room, and `outside` last.
var said := {}  ## Lines that belong to a set of things: {set: {key: line}}.
var _planters := {}
var _layers := {}
var _widest := 0
var _suits := {}


## Entries that are built but not open to players yet, by id. For tests and pictures: set it before the game starts.
static var early := []
var coming := []  ## Plants that grow wild in a place players can't go to yet. A list of trees may name one.


## Whether players can go to one of the places in data/places, for what comes with it but is written down elsewhere, such as
## a dish.
static func is_open(place: String) -> bool:
	return place in early or Places.of(place).is_empty() or Places.of(place).place.phase == "first"


func _init(path := "res://data/content.json", phase := "first") -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	rules = data.rules
	for group: String in ["places", "plants", "objects", "creatures", "wonders", "secrets", "people", "choices"]:
		var into: Dictionary = get(group)
		for entry: Dictionary in data[group]:
			if phase == "release" or entry.phase == "first" or entry.id in early:
				into[entry.id] = entry
	for id: String in Places.ALL:
		var entry: Dictionary = Places.of(id).place.merged({"id": id, "walk_in_from": Places.of(id).behind, "neighbours": []} if Places.of(id).has("behind") else {"id": id})
		if path == "res://data/content.json" and (phase == "release" or entry.phase == "first" or id in early):
			places[id] = entry
	for entry: Dictionary in data.plants:  # One that grows wild in a place comes with it, so that no book hints at it before.
		if places.has(entry.get("with", "")):
			plants[entry.id] = entry
		elif entry.has("with"):
			coming.append(entry.id)
	for entry: Dictionary in data.people:
		if places.has(entry.get("with", "")):
			people[entry.id] = entry
	Sites.add_to(objects)
	for entry: Dictionary in rules.terraces:
		if phase == "release" or entry.phase == "first":
			terraces[entry.id] = entry
	for id: String in PATCHES:
		terraces[id] = {"id": id, "tiles": tiles_in(id).size(), "opens": null, "where": "further along", "phase": "first"}
	if path == "res://data/content.json":
		_read_sets()


func _read_sets() -> void:
	var kinds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/home/sets.json"))
	sets = kinds.sets
	outside = kinds.outside
	for file: String in HOME_SETS:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/home/%s.json" % file))
		said[file] = data.say
		for thing: Dictionary in data.things:
			thing.phase = "first"
			thing.set = file
			objects[thing.id] = thing
			for pocket: Dictionary in sets:
				if pocket.id == thing.get("pocket", file):
					pocket.things.append(thing.id)
	_sort_for_inside(kinds)
	Sites.add_to(objects)  # Once more, for the large things among these.
	Hanging.add_to(objects)
	Layered.learn(objects)
	_layers = {}


func _sort_for_inside(kinds: Dictionary) -> void:
	var first := {}
	var joining := []
	for pocket: Dictionary in sets:
		var here := pocket.duplicate()
		here.things = pocket.things.filter(func(id: String) -> bool: return id not in outside.things)
		here.picture = kinds.inside_pictures.get(pocket.id, pocket.picture)
		if pocket.id == "indoors":
			first = here
		elif pocket.id in kinds.inside_joins:
			joining.append_array(here.things)
		else:
			inside.append(here)
	first.things.append_array(joining)
	inside.push_front(first)
	inside.append(outside)


## The words that came with the sets, put where the rest of the game looks for them.
func give_words(words: Dictionary) -> void:
	for id: String in objects:
		var thing: Dictionary = objects[id]
		if thing.has("about"):
			words.objects[id] = thing.about
		if thing.get("big", false) and thing.has("set"):
			words.objects[Sites.MARK + id] = words.objects.site_hut
		if thing.has("try"):
			words.guide["use_" + id] = thing.try
	Hanging.give_words(words)


var _dated: Variant = null


## Everything that is learnt on a day of its own, the earliest first.
func by_day() -> Array:
	if _dated == null:
		var place := {}
		for id: String in objects:
			if objects[id].has("day") and objects[id].get("from") != "reward":
				place[id] = int(objects[id].day) * 1000 + place.size()
		_dated = place.keys()
		_dated.sort_custom(func(a: String, b: String) -> bool: return place[a] < place[b])
	return _dated


## The garden of a shell in data/shells.json that has patches of its own: {level: [Rect2i, ...]}, and what can be laid beside
## them. Two shells may use the same squares, since no home is on both. The ids are permanent like those above.
static var PATCHES := _patches("parts")
static var PATCH_LAND := _patches("land")
static var _round := {}  ## Level of PATCHES to the rectangle round all of it.


static func _patches(what: String) -> Dictionary:
	var out := {}
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/shells.json"))
	for n: String in all:
		if all[n] is Dictionary:
			for level: String in all[n].get(what, {}):
				out[level] = all[n][what][level].map(func(r: Array) -> Rect2i: return Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])))
	return out


## The rectangle a level fills, or the one round it when it has a shape of its own. Ask has_tile() whether a square is on it.
static func rect_of(level: String) -> Rect2i:
	if TERRACE_RECTS.has(level):
		return TERRACE_RECTS[level]
	if not PATCHES.has(level):
		return ROOM_RECTS.get(level, Rect2i())
	if not _round.has(level):
		_round[level] = PATCHES[level].reduce(func(a: Rect2i, b: Rect2i) -> Rect2i: return a.merge(b))
	return _round[level]


## The rectangles a level is made of. They don't overlap.
static func parts_of(level: String) -> Array:
	return PATCHES[level] if PATCHES.has(level) else [rect_of(level)]


static func has_tile(level: String, tile: Vector2i) -> bool:
	if TERRACE_RECTS.has(level):  # Asked hundreds of times a frame.
		return TERRACE_RECTS[level].has_point(tile)
	return parts_of(level).any(func(r: Rect2i) -> bool: return r.has_point(tile))


## Every square of it, without what was laid beside it.
static func tiles_in(level: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r: Rect2i in parts_of(level):
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				out.append(Vector2i(x, y))
	return out


## Every piece of garden there is on any shell.
static func gardens() -> Array:
	return TERRACE_RECTS.keys() + PATCHES.keys()


static func land_rects(level: String, open := []) -> Array:
	return LAND_RECTS[level] if LAND_RECTS.has(level) and not is_patched(open) else PATCH_LAND.get(level, [])


## Whether a home with this ground is on a shell with patches of its own. They come after the first garden, which all have.
static func is_patched(open: Array) -> bool:
	return open.size() > 1 and PATCHES.has(open[-1])


## The next stop on the shortest way along the coast from one place to another.
func way_to(from: String, to: String) -> String:
	var came := {from: ""}
	var ahead := [from]
	while not ahead.is_empty() and not came.has(to):
		var at: String = ahead.pop_front()
		for next: String in ways_from(at):
			if not came.has(next):
				came[next] = at
				ahead.append(next)
	if not came.has(to) or from == to:
		return from
	while came[to] != from:
		to = came[to]
	return to


func neighbours(place: String) -> Array:
	return places[place].neighbours.filter(func(id: String) -> bool: return places.has(id))


## The same and any place out at sea that is reached from there. Such a place names the landing beside it, and that one doesn't
## name it back: nothing that looks round for somewhere to go comes upon it by itself. See core/bay.gd.
func ways_from(place: String) -> Array:
	var near := neighbours(place)
	return near + landings().filter(func(id: String) -> bool: return id not in near and place in places[id].neighbours)


## The places the crab stops at. The others are reached on foot from one of these.
func landings() -> Array:
	return places.keys().filter(func(id: String) -> bool: return not places[id].has("walk_in_from"))


## The place further in from a landing, or "".
func inland_of(landing: String) -> String:
	for id: String in places:
		if places[id].get("walk_in_from", "") == landing:
			return id
	return ""


## Where the crab waits for somebody who is at a place, or "" if nobody can go there.
func landing_of(place: String) -> String:
	while places.has(place) and places[place].has("walk_in_from"):
		place = places[place].walk_in_from
	return place if places.has(place) else ""


## Every place behind a landing, the nearest first.
func further(landing: String) -> Array:
	var out := []
	var from := [landing]
	while not from.is_empty():
		var one: String = from.pop_front()
		for id: String in places:
			if places[id].get("walk_in_from", "") == one:
				out.append(id)
				from.append(id)
	return out


func size_of(id: String, turn: int) -> Vector2i:
	var size: Array = objects.get(id, {}).get("size", [1, 1])
	return Vector2i(int(size[1]), int(size[0])) if turn % 2 else Vector2i(int(size[0]), int(size[1]))


## The most tiles that anything reaches along one side. Nothing further from its corner than that can cover a tile.
func widest() -> int:
	if _widest == 0:
		_widest = 1
		for id: String in objects:
			var size := size_of(id, 0)
			_widest = maxi(_widest, maxi(size.x, size.y))
	return _widest


## Every plant and then every thing that would do for what an animal wants, as in Names.fits(), in order: {id: true}.
func that_suit(want: Dictionary) -> Dictionary:
	var key := "%s %s" % [want.get("plant", ""), want.get("tag", "")]
	if not _suits.has(key):
		_suits[key] = {}
		for id: String in plants.keys() + objects.keys():
			if Names.fits(self, id, want):
				_suits[key][id] = true
	return _suits[key]


func is_ground(id: String) -> bool:
	return layer_of(id) == GROUND


## SOLID stands there, GROUND lies under that, LAND is a square of the garden itself, a RIM lies along one side of a tile,
## between it and the next, and a SURFACE is what the ground there is made of (core/groundwork.gd), under all the others.
## HOUSE is a square of a room, with its walls and roof (core/house.gd), round and over them. WALL hangs on one of those
## walls (core/hanging.gd).
func layer_of(id: String) -> int:
	if _layers.is_empty():  # Asked of everything in the garden many times a frame.
		_layers[House.ID] = HOUSE  # Never in a pocket or a hand, so it is not among the objects.
		for known: String in objects:
			var tags: Array = objects[known].get("tags", [])
			_layers[known] = GROUND if "ground" in tags else (LAND if "land" in tags else (RIM if "rim" in tags else (SURFACE if "surface" in tags else (WALL if "wall" in tags else SOLID))))
	return _layers.get(id, SOLID)


## The terrace that boards laid here would belong to, or "". `open` is the ground of the home that is asked about: shells
## with patches of their own have other ground on the same squares. Land.level_at() fills it in.
static func land_level(tile: Vector2i, open := []) -> String:
	for id: String in open if is_patched(open) else LAND_RECTS.keys():
		for r: Rect2i in land_rects(id, open):
			if r.has_point(tile):
				return id
	return ""


static func land_tiles(level: String, open := []) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r: Rect2i in land_rects(level, open):
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				out.append(Vector2i(x, y))
	return out


## Holds a plant in each of its cells.
func is_planter(id: String) -> bool:
	if _planters.is_empty():  # Asked of everything in the garden once a second.
		for known: String in objects:
			_planters[known] = "planter" in objects[known].get("tags", [])
	return _planters.get(id, false)


func name_of(id: String) -> String:
	for group: Dictionary in [plants, objects, places, creatures, people]:
		if group.has(id):
			return group[id].name
	return "Covered crate"


## A name inside a sentence with its little word in front: "an arbour", "some stone steps", "some taro", "a grass tree".
## An object whose name is of several says so with "many" in the data, or gives the words it wants there.
func some_of(id: String) -> String:
	var name := name_of(id).to_lower()
	var many: Variant = objects.get(id, {}).get("many", false)
	if many is String:
		return many
	if many or plants.has(id) and "tree" not in plants[id].tags:
		return "some " + name
	return a(name)


static func a(name: String) -> String:
	return ("an " if name.left(1).to_lower() in ["a", "e", "i", "o", "u"] else "a ") + name


## "limes", "limes and roots", "limes, roots and berries".
static func listed(of: Array, last := "and") -> String:
	return " ".join([", ".join(of.slice(0, -1)), last, of[-1]]) if of.size() > 1 else "".join(of)


## A place's name inside a sentence: "the Sounding Caves".
func place_in(id: String) -> String:
	var name := name_of(id)
	return "the " + name.substr(4) if name.begins_with("The ") else name
