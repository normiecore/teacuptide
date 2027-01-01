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
static func stand(sim: Sim, who: String) -> Array:
	return AT.get(keeps(sim, who), [])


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
