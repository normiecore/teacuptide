class_name StoryWear
extends RefCounted
## What somebody has on because of something the player made for them in the main story. It is theirs for good: it isn't in the
## player's basket, and a hat goes on top of it. look/models/outfit.gd draws it.


## As Wardrobe.on() gives it, or {}.
static func on(sim: Sim, id: String) -> Dictionary:
	if id != "walter" or not Story.on:
		return {}
	var out := {}
	if StoryJobs.is_done(sim, "walter_blanket"):
		out.wrap = {"colours": Weaving.tidy(StoryJobs.of(sim, "walter_blanket").get("colours"))}
	elif StoryJobs.is_done(sim, "walter_tie"):  # Under the blanket there is no room to see it.
		var look: Variant = StoryJobs.of(sim, "walter_tie").get("look")
		out.tie = {"dye": str(look.get("dye", "")) if look is Dictionary else ""}
	return out
