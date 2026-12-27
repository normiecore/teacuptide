class_name Shade
extends RefCounted
## A tall tree that has grown up keeps the sun off the eight squares round it, on its own level. The soil there stays damp, so
## what is planted beside it never waits to be watered. It goes on by itself, also while nobody is here. Only out in the garden.
## Nothing is saved: it is worked out from where the trees stand. The picture is in world/home.gd, the words in play/links.gd.

const ALSO := ["banana"]  ## Not a tree by its tags, and as good as one to stand under.


static func gives(sim: Sim, id: String) -> bool:
	var tags: Array = sim.content.plants.get(id, {}).get("tags", [])
	return id in ALSO or "tree" in tags and "tall" in tags


## The grown trees in the garden.
static func trees(sim: Sim) -> Array:
	return [] if Rooms.is_inside(sim) else sim.state.home.plants.filter(func(p: Dictionary) -> bool: return gives(sim, p.id) and sim.is_grown(p))


## The squares round this tree, its own too, where its shade falls.
static func under(sim: Sim, tree: Dictionary) -> Array:
	var out := []
	var at := Sim.tile_of(tree)
	var level := sim.terrace_of(at)
	for x in range(-1, 2):
		for y in range(-1, 2):
			if sim.terrace_of(at + Vector2i(x, y)) == level:
				out.append(at + Vector2i(x, y))
	return out


## Whether one of these trees (from `trees`) shades this square. A tree has no use for its own.
static func over(sim: Sim, from: Array, tile: Vector2i) -> bool:
	return from.any(func(tree: Dictionary) -> bool:
		var gap := (Sim.tile_of(tree) - tile).abs()
		return maxi(gap.x, gap.y) == 1 and sim.terrace_of(Sim.tile_of(tree)) == sim.terrace_of(tile))


## Whether something that is still growing stands under a tree.
static func helps(sim: Sim) -> bool:
	var from := trees(sim)
	return not from.is_empty() and sim.state.home.plants.any(func(p: Dictionary) -> bool: return not sim.is_grown(p) and over(sim, from, Sim.tile_of(p)))
