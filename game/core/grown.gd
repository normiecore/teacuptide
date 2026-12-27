class_name Grown
extends RefCounted
## How far the giant crab has grown. As it came from its egg it carries three terraces. When a garden is well past full its
## shell grows, behind and beside, and there is ground on that: first the back step, then the left shoulder, and with the
## second swelling the right shoulder and a ledge along each side. Its face, its claws, the ladder, the rod and the barnacle
## stay where they are, and so does every tile there was.
##
## What each terrace takes is in data/content.json. Those from here come one at a time, each as a ledge of bare shell first
## (core/ledge.gd). Nothing is saved for the shell: it goes by which terraces are open and which is a ledge.

const FIRST := "terrace_4"  ## With it comes the first swelling,
const SECOND := "terrace_5"  ## and with this the second.
const GROUND := ["terrace_4", "terrace_5", "terrace_6", "terrace_7", "terrace_8"]
const FURTHER := [0.0, 7.0, 9.0]  ## Metres further out that it turns round near a shore, so that its shell clears the beach.


## 0 as it always was, 1 and 2.
static func stage(terraces: Array) -> int:
	return 2 if SECOND in terraces else 1 if FIRST in terraces else 0


## The same with the ledge that is there or on its way.
static func of(terraces: Array, state: Dictionary) -> int:
	return stage(terraces + [Ledge.at(state)])


## How far the shell has come now: 1.4 is almost half way from the first swelling to the second.
static func amount(terraces: Array, state: Dictionary, now: float) -> float:
	var out := stage(terraces)
	return out + Ledge.extent(state, now) if of(terraces, state) > out else float(out)


## Whether anything stands, lies or grows on ground that older builds don't know. See SaveFile.version_of().
static func is_lived_on(home: Dictionary) -> bool:
	for list: String in ["items", "plants"]:
		for thing: Variant in home.get(list, []):
			if thing is Dictionary and thing.get("tile") is Array and thing.tile.size() == 2 and thing.tile.all(Mend.is_number) and is_new(House.down(Vector2i(int(thing.tile[0]), int(thing.tile[1])))):
				return true
	return false


static func is_new(tile: Vector2i) -> bool:
	return GROUND.any(func(id: String) -> bool: return Content.TERRACE_RECTS[id].has_point(tile))


## How many squares of house there may be: about as much of the garden as before.
static func houses(terraces: Array) -> int:
	return House.MOST + 5 * terraces.filter(func(id: String) -> bool: return id in GROUND).size()
