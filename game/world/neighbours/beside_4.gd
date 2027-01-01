extends RefCounted
## Where the wombat is while she and the old turtle make it up (data/story/beside_4.json), and whether the turtle is needed on Long
## Sand for it. play/story/beside_4.gd moves her on. Otherwise both keep to their own day.

const SAND := "long_sand"
const WAITS := {"doris_face": [Vector2i(8, 7), 0.5], "doris_leave": [Vector2i(7, 4), 0.3]}  ## With her spade, or with the rock, on the way down.
const BY_HER := Vector2i(12, 10)  ## Beside the turtle.
const TURNED := 0.46
const WITH_HER := ["agnes_sat", "agnes_line", "agnes_ring"]  ## What is done while the turtle looks on.


static func _is_open(sim: Sim, job: String) -> bool:
	return StoryJobs.is_open(sim, StoryJobs.by_id(job))


## Whether the turtle comes up tonight because there is something to do with her.
static func wants(sim: Sim, _who: String) -> bool:
	return Story.on and WITH_HER.any(func(job: String) -> bool: return _is_open(sim, job))


## Which of the two ways she went about it, once she has set off for the beach: "doris_face", "doris_leave" or "".
static func _way(sim: Sim) -> String:
	for job: String in WAITS:
		if _is_open(sim, job):
			return job
	return ""


static func has_gone(sim: Sim) -> bool:
	return WAITS.keys().any(func(job: String) -> bool: return StoryJobs.is_done(sim, job))


## The place somebody is kept in now, or "".
static func where(sim: Sim, id: String) -> String:
	if id != "doris" or not Story.on or not (sim.by_dusk or sim.by_night):
		return ""
	if _way(sim) != "" or has_gone(sim) and not Deeds.met(sim, [{"heard": "agnes:enough"}]) or _is_open(sim, "agnes_line"):
		return SAND
	return ""


static func here(sim: Sim, place: String, _light: String) -> Dictionary:
	if place != SAND or where(sim, "doris") != SAND:
		return {}
	var way := _way(sim)
	if way != "":
		return {"doris": {"at": WAITS[way][0], "yaw": WAITS[way][1]}}
	return {"doris": {"at": BY_HER, "yaw": TURNED, "acts": [["", 9.0], ["nod", 3.0], ["", 7.0], ["pat", 3.0]]}}
