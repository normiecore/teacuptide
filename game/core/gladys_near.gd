class_name GladysNear
extends RefCounted
## How far it has come with P., who lives on another crab, while the story is on (data/story/beside_6.json): the lighthouse is lit of an
## evening, somebody far out waves a lamp, the player waves back, and rows over to fetch them for tea.
## Kept as steps that have been seen. play/story/beside_6.gd, play/pastimes/wave.gd and play/pastimes/sailing.gd go by it.

const LIGHT := "lighthouse"
const LIT := "story:lit"
const WAVED := "story:p_waved"
const ROWED := "story:p_rowed"
const LETTERS := 8  ## The one that asks whether that light was the player's.


static func knows_them(sim: Sim) -> bool:
	return Favours.is_told(sim, "r_p")


## The lighthouse in this garden, if it is lit, or {}.
static func lit(sim: Sim) -> Dictionary:
	for item: Dictionary in sim.state.home.items:
		if item.id == LIGHT and sim.is_on(item):
			return item
	return {}


static func is_evening(light: String) -> bool:
	return light in ["dusk", "night"]


## Whether a window stands far out on the sea. On every such evening, also once they have been to tea.
static func is_seen(sim: Sim, light: String) -> bool:
	return Story.on and is_evening(light) and sim.seen(LIT) and int(Tides.of(sim).letters) >= LETTERS and not lit(sim).is_empty() and not Folk.is_aboard(sim, "p")


## Whether that is waiting for the player to wave for the first time.
static func asks_for_a_wave(sim: Sim, light: String) -> bool:
	return is_seen(sim, light) and not sim.seen(WAVED) and not knows_them(sim)


## Whether she lies near enough to row to. At any hour: she waits until somebody comes.
static func is_near(sim: Sim) -> bool:
	return Story.on and sim.seen(WAVED) and not sim.seen(ROWED) and not knows_them(sim) and not Folk.is_aboard(sim, "p")


static func has_answered(sim: Sim) -> bool:
	return not Tides.of(sim).get("replies", {}).is_empty()


## They come up the ladder with the player.
static func comes_to_tea(sim: Sim) -> void:
	sim.mark_seen(ROWED)
	if not Folk.is_aboard(sim, "p"):
		Folk.board(sim, "r_p")
