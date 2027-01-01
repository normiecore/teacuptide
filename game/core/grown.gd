class_name Grown
extends RefCounted
## How far the giant crab has grown. As it came from its egg it carries three terraces. As it gets about its shell grows,
## behind or beside, and there is ground on that: with the first swelling the back step, with the second a shoulder and a
## ledge along each side. The player picks which comes when. Its face, its claws, the ladder, the rod and the barnacle
## stay where they are, and so does every tile there was.
##
## These come one at a time, each as a ledge of bare shell first (core/ledge.gd). Nothing is saved for the shell: it goes by which terraces are open and which is a ledge.

const FIRST := "terrace_4"  ## With it comes the first swelling,
const SECOND := ["terrace_5", "terrace_6", "terrace_7", "terrace_8"]  ## and with any of these the second.
const GROUND := ["terrace_4", "terrace_5", "terrace_6", "terrace_7", "terrace_8"]
const LATER := ["terrace_9", "terrace_10", "hill_1", "hill_2", "hill_3", "hill_4", "hill_5", "hill_6", "hill_7", "hill_8"]  ## On a shell it moves into (core/shell.gd). It never comes as a ledge.
const FURTHER := [0.0, 7.0, 9.0, 11.0]  ## Metres further out that it turns round near a shore, so that its shell clears the beach.


## 0 as it always was, 1 and 2.
static func stage(terraces: Array) -> int:
	return 2 if SECOND.any(func(id: String) -> bool: return id in terraces) else 1 if FIRST in terraces else 0


## The same with the ledge that is there or on its way, and from 3 on the shells it moves into.
static func of(terraces: Array, state: Dictionary) -> int:
	return Shell.nth(state) + 1 if Shell.has_moved(state) else stage(terraces + [Ledge.at(state)])


## How far the shell has come now: 1.4 is almost half way from the first swelling to the second. A side that needs the
## second goes through the first on its way.
static func amount(terraces: Array, state: Dictionary, now: float) -> float:
	var out := stage(terraces)
	return lerpf(out, of(terraces, state), Ledge.extent(state, now))


## How many metres further out it has to go round, by CrabModel.grown.
static func further(grown: int) -> float:
	return Shell.NEWER[grown - 1].far if Shell.NEWER.has(grown - 1) else FURTHER[mini(grown, FURTHER.size() - 1)]


## Whether anything stands, lies or grows on ground that older builds don't know. See SaveFile.version_of().
static func is_lived_on(home: Dictionary) -> bool:
	for list: String in ["items", "plants"]:
		for thing: Variant in home.get(list, []):
			if thing is Dictionary and thing.get("tile") is Array and thing.tile.size() == 2 and thing.tile.all(Mend.is_number) and is_new(House.down(Vector2i(int(thing.tile[0]), int(thing.tile[1])))):
				return true
	return false


static func is_new(tile: Vector2i) -> bool:
	return (GROUND + LATER).any(func(id: String) -> bool: return Content.TERRACE_RECTS[id].has_point(tile))  # Where gardens have shapes of their own, the shell itself says it (SaveFile.version_of).


## How many squares of house there may be: about as much of the garden as before.
static func houses(terraces: Array) -> int:
	var patches := terraces.filter(func(id: String) -> bool: return Content.PATCHES.has(id)).reduce(func(n: int, id: String) -> int: return n + Content.tiles_in(id).size(), 0) as int
	return House.MOST + 5 * terraces.filter(func(id: String) -> bool: return id in GROUND or id in LATER).size() + 5 * mini(patches / 30, GROUND.size() + 2)


## Ground that only a shell it moves into has.
static func is_later(id: String) -> bool:
	return id in LATER or Content.PATCHES.has(id)
