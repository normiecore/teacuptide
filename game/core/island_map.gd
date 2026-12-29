class_name IslandMap
extends RefCounted
## What the map of the island knows (ui/map_view.gd): the places the player has found, the beaches they can ask the crab for
## without having been there, and who has something for them where. Whatever hasn't been found is left out altogether, so that
## nothing on the map says how much more there is, or where.

const READY := 3  ## With fewer places than this, a list says it quicker.
const SEEN := "map_"  ## Before the id of a place, in state.steps_seen: the map has cleared over it.


static func found(sim: Sim) -> Array:
	return sim.content.places.keys().filter(func(p: String) -> bool: return sim.been_to(p))


## The same for somebody at a friend's home: what they have found for themselves, and the beach the friend's crab is at, since
## they can see that. Which other places the friend has found stays with the friend.
static func found_on_visit(mine: Sim, beach: String) -> Array:
	return mine.content.places.keys().filter(func(p: String) -> bool: return mine.been_to(p) or p == beach)


static func is_ready(sim: Sim) -> bool:
	return found(sim).size() >= READY


## The beaches next to this one where nobody has been yet.
static func beyond(sim: Sim) -> Array:
	return sim.can_go().filter(func(p: String) -> bool: return not sim.been_to(p))


## Who has something for the player, at each place they have found: {place: who}, as in Quests.face. Never what it is.
static func news(sim: Sim, words: Dictionary) -> Dictionary:
	var out := {}
	for task: Dictionary in Tasks.open(sim, words):
		var to := Tasks.leads_to(sim, task)
		if to.who != "" and not to.who.begins_with("thing:") and to.place != "" and not out.has(to.place) and sim.been_to(to.place):
			out[to.place] = to.who
	return out


## The middle of a place, in the world. Any place the crab doesn't stop at lies behind its landing, however far in.
static func spot(place: String) -> Vector3:
	var from: Vector2i = Shore.ORIGIN.get(place, Vector2i.ZERO)
	return Island.landing(place) * Vector3(from.x, 0.0, from.y)
