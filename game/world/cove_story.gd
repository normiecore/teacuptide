class_name CoveStory
extends RefCounted
## Where people of Washing Cove are while the side stories of the post, of eleven boats and of whoever came back go on
## (data/story/beside_4.json and beside_5.json). What is done there is in play/story/dots_round.gd, elevenths.gd and tams_goes.gd.
## Nothing here holds while the story is off.

const PLACE := "washing_cove"
const WALL := [10.5, 2.0]  ## The low wall by the gardener's house, on the grid of the cove. It is two tiles long.
const WALL_HIGH := 0.40
const SHOES := [3.35, 11.55]
## Where somebody is for each thing that keeps them: the tile they go to, which way they face and, if it isn't the middle of the tile, where.
const AT := {
	"wall": [Vector2i(10, 3), 0.1, Vector2(10.55, 2.06)],
	"feet": [Vector2i(4, 12), 0.1, Vector2(4.1, 12.42)],
	"door": [Vector2i(3, 1), -2.1],
}
const BY_OLIVE: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, -1), Vector2i(0, 1)]  ## Where Tam folds, from where Olive stands.
const SAND := "long_sand"
## Whoever came back, in each place where there is something to try, and then where there is nothing that has to be known.
const TRIES := {"tam_bread": PLACE, "tam_pots": PLACE}
const TAM := {PLACE: [Vector2i(7, 7), 0.2], Hill.TOWN: [Vector2i(8, 11), 0.3]}
const HELPS := [[PLACE, Vector2i(4, 6), 0.5], [PLACE, Vector2i(10, 8), 0.7], [Hill.TOWN, Vector2i(8, 11), 0.3]]  ## At Hetty's, at Maud's and up the hill.
const HELPS_AT := "story:tam_at_%d"  ## Seen once one of them has been chosen.
const BAKERY := [Vector2i(4, 6), 0.5]
const WREN := [Vector2i(10, 11), -0.9]  ## Beside Fitch, on Long Sand.


static func _is_open(sim: Sim, id: String) -> bool:
	return StoryJobs.is_open(sim, StoryJobs.by_id(id))


## What keeps somebody now: a key of AT, "in" for gone indoors, or "".
static func keeps(sim: Sim, who: String) -> String:
	if not Story.on or who != "postie":
		return ""
	if StoryJobs.is_done(sim, "dot_last"):
		return "" if StoryJobs.has_left(sim, "dot_last") else "in"
	if Favours.is_told(sim, "m_dot_last"):
		return "door"
	if Favours.is_told(sim, "m_dot_off") and not Favours.is_told(sim, "m_dot_same") and not Deeds.met(sim, [{"slept_on": "m_dot_off"}, {"job": "dot_evening"}]):
		return "feet" if Favours.is_told(sim, "m_dot_off:feet") else "wall"
	return ""


## As Passers.HOME, or [] where the story has nothing to say about it.
static func stand(sim: Sim, who: String, place: String) -> Array:
	if not Story.on:
		return []
	if who == "tam":
		var chosen := helps(sim)
		if chosen >= 0:
			return [HELPS[chosen][1] + _from(place), HELPS[chosen][2]] if HELPS[chosen][0] == place else []
		if place == PLACE and _may_know(sim):
			return BAKERY
		return TAM.get(place, [])
	if who == "boat_child" and place == SAND:
		return WREN
	return AT.get(keeps(sim, who), []) if place == PLACE else []


static func _from(place: String) -> Vector2i:
	return Shore.ORIGIN[Hill.TOWN] if place == Hill.TOWN else Vector2i.ZERO


## Which of the three Tam went to, or -1.
static func helps(sim: Sim) -> int:
	for i in HELPS.size():
		if sim.seen(HELPS_AT % i):
			return i
	return -1


static func _may_know(sim: Sim) -> bool:
	return Favours.is_told(sim, "m_fitch_blank") and not StoryJobs.is_done(sim, "tam_place")


## Whoever is somewhere for the sake of one of these stories, beside those who are there today.
static func also(sim: Sim, place: String, here: Array) -> Array:
	if not Story.on:
		return here
	var who := ""
	if Folk.is_known(sim, "tam") and "tam" not in here:
		var tries: bool = TRIES.keys().any(func(job: String) -> bool: return TRIES[job] == place and _is_open(sim, job)) \
				or place == PLACE and Favours.is_told(sim, "m_tam_told") and not Favours.is_told(sim, "m_tam_tries")
		var chosen := helps(sim)
		if tries or place == PLACE and _may_know(sim) or chosen >= 0 and HELPS[chosen][0] == place and (HillStory.is_early(sim) or not StoryJobs.has_left(sim, "tam_place")):
			who = "tam"
	if place == SAND and _is_open(sim, "fitch_way_b") and "mapmaker" in here and "boat_child" not in here:
		who = "boat_child"
	return here + [who] if who != "" else here


## Tam is up at the pool for the towels. The pool's people stand on the river's grid, as Olive does.
static func by_pool(s: Shore, sim: Sim) -> void:
	if not Story.on or not s.people.has("olive") or not Folk.is_known(sim, "tam") or not _is_open(sim, "tam_towels"):
		return
	var tam: PersonModel = s.people.get("tam")
	s.people.erase("tam")  # While a place is looked for.
	if tam == null:
		tam = FolkModels.today(FolkModels.make(s._look, "tam"), "tam", sim)
		s.add_child(tam)
	for off in BY_OLIVE:
		if s.landing().can_walk(s.spot("olive") + off):
			s.stands.tam = s.spot("olive") + off - s._origin
			break
	s.people.tam = tam
	s.stands.get_or_add("tam", s.spot("olive") - s._origin)
	tam.position = s.at(s.spot("tam"))
	tam.rotation.y = 0.3


## Puts somebody who has come there as they are to be: on the wall, or up to the ankles.
static func settle(s: Shore, sim: Sim, who: String) -> void:
	var p: PersonModel = s.people[who]
	var how := keeps(sim, who)
	if how == "in":
		p.visible = false
	if not AT.has(how):
		return
	p.rotation.y = AT[how][1]
	if AT[how].size() < 3:
		return
	var x: float = AT[how][2].x - 7.5
	var z: float = AT[how][2].y - 7.5
	p.position = Vector3(x, s.floor_at(x, z), z)
	if how == "wall":
		p.action = "sit"
		p.position.y += WALL_HIGH - 0.22
