class_name ShoreLetters
extends RefCounted
## Where the letters in bottles lie while the story is on, besides those the tide brings every few days (core/tides.gd): one on each
## shore from the first landing on, and one at home as each of parts 2 to 5 begins. Each lies there until it is picked up, so none
## can be missed. Which one it is doesn't go by where it lay: they are read in their order.
## Saved in state.story.letters_at as {where: true} for those picked up. play/story/beside_6.gd draws them.

const SHORES := ["long_sand", "grass_shoulder", "river_mouth", "washing_cove", "sounding_caves", "green_pool"]
const HOME := "part_%d"


## In a home that was further on before there was any of this, as many shores have had theirs as there are letters read.
static func of(sim: Sim) -> Dictionary:
	var s := Story.of(sim)
	if not s.has("letters_at"):
		var had := {}
		for place: String in SHORES:
			if sim.been_to(place) and had.size() < int(Tides.of(sim).letters):
				had[place] = true
		for part in range(2, Story.LAST + 1):
			if Story.has_begun(sim, part):
				had[HOME % part] = true
		s.letters_at = had
	return s.letters_at


static func has_more(sim: Sim) -> bool:
	return int(Tides.of(sim).letters) < int(Tides._data.letters)


## Whether one lies on this shore. Nothing on the very first evening, which has enough in it.
static func lies_on(sim: Sim, place: String) -> bool:
	return Story.on and place in SHORES and not sim.is_first_visit() and has_more(sim) and not of(sim).has(place)


## Which of those at home lies there now, or "". Never two at once.
static func at_home(sim: Sim) -> String:
	if Story.on and not sim.is_first_visit() and has_more(sim):
		for part in range(2, Story.LAST + 1):
			if Story.has_begun(sim, part) and not of(sim).has(HOME % part):
				return HOME % part
	return ""


## It has been picked up. Returns what Tides.meet does.
static func pick(sim: Sim, where: String, now: float) -> Dictionary:
	of(sim)[where] = true
	return Tides.reads(sim, now)


static func mend(story: Dictionary, said: PackedStringArray) -> void:
	if not story.has("letters_at"):
		return
	if not story.letters_at is Dictionary:
		said.append("story.letters_at")
		story.erase("letters_at")
		return
	for where: Variant in story.letters_at.keys():
		if not story.letters_at[where] is bool:
			said.append("story.letters_at.%s" % where)
			story.letters_at[where] = true
