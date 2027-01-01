extends RefCounted
## Where the gull, the wombat and the quokka with the jokes are while the fourth part of the main story needs them somewhere (core/story.gd).
## play/story/part_4.gd moves them on. Whoever isn't needed is left to their own day.

const SHOULDER := "grass_shoulder"
const STOPS := [Vector2i(5, 10), Vector2i(3, 7), Vector2i(4, 3)]  ## At the river mouth, one after another on his way home.
const BY_DOOR := Vector2i(16, 3)
const DORIS_AT := [Vector2i(6, 5), Vector2i(13, 10), Vector2i(16, 6), Vector2i(17, 3)]  ## Beside each hole, and then at the door.
const AFTER := Vector2i(15, 4)  ## Once it has been opened to her.
const BY_CRAB := Vector2i(8, 12)
const SANDS := Vector2i(12, 12)  ## At Long Sand, with the rope.

static var is_home := false  ## He has just got there with the player behind him, and it isn't written down yet.
static var stop := -1  ## How far he has gone on his way home while he is followed. It starts again if the player leaves.


## The place somebody is kept in now, or "".
static func where(sim: Sim, id: String) -> String:
	if not Story.on or not Story.has_begun(sim, 4):
		return ""
	match id:
		"sid":
			return _sid(sim)
		"doris":
			return _doris(sim)
		"nettle":
			return "home" if _is_open(sim, "rope_1") or _is_open(sim, "rope_2") else ""
	return ""


static func _is_open(sim: Sim, job: String) -> bool:
	return StoryJobs.is_open(sim, StoryJobs.by_id(job))


static func _sid(sim: Sim) -> String:
	if stop >= 0:
		return "river_mouth"
	if _is_open(sim, "tow_sid") or _is_open(sim, "look_on"):  # He flew the rope across.
		return "long_sand"
	if _is_open(sim, "sid_carry") or _is_open(sim, "sid_towel"):
		return "" if sim.creature_step("gull") == "settled" and sim.state.home.items.any(func(i: Dictionary) -> bool: return "perch" in sim.content.objects.get(i.id, {}).get("tags", [])) else "home"  # He has a post there already.
	if _is_open(sim, "tidy"):
		return SHOULDER
	return SHOULDER if (is_home or Named.did(sim, "sid", "followed") > 0) and not Deeds.met(sim, [{"heard": "doris:hers"}]) else ""


static func _doris(sim: Sim) -> String:
	if _is_open(sim, "packing"):
		return "home"
	if _is_open(sim, "restless"):
		return SHOULDER
	return SHOULDER if StoryJobs.is_done(sim, "basket") and not Deeds.met(sim, [{"heard": "doris:hers"}]) else ""


static func here(sim: Sim, place: String, _light: String) -> Dictionary:
	var out := {}
	for id: String in ["sid", "doris", "nettle"]:
		if Named.all().has(id) and where(sim, id) == place and place != "":
			var to := _spot(sim, id, place)
			if not to.is_empty():
				out[id] = to
	return out


static func _spot(sim: Sim, id: String, place: String) -> Dictionary:
	if place == "home":
		return PoolDays._at_home(sim, {"sid": 2, "doris": 4, "nettle": 6}[id], [["pat", 4.0], ["", 5.0]] if id == "doris" else [])
	if id == "sid":
		match place:
			"river_mouth":
				return {"at": STOPS[mini(stop, STOPS.size() - 1)], "yaw": 0.4, "acts": [["laugh", 2.5], ["", 6.0]]}
			"long_sand":
				return {"at": SANDS, "yaw": 0.6}
		return {"at": BY_DOOR, "yaw": 0.7}
	if _is_open(sim, "restless"):
		return {"at": BY_CRAB, "yaw": 0.5}
	var on := 0
	while on < 3 and StoryJobs.is_done(sim, "hole_%d" % (on + 1)):
		on += 1
	return {"at": DORIS_AT[on], "yaw": PI if on == 3 else 0.3, "acts": [["dig", 3.0], ["", 3.0]] if on < 3 else []}
