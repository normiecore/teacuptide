class_name IdeaKinds
extends RefCounted
## What kind of thing each idea is, for the sign beside it: go somewhere, find, meet, make, grow, cook, an animal, a crab,
## try something, or wait. A new idea belongs in here too. One that is missing gets the nearest sign, and a test says so.

const OF := {
	"go": ["ashore", "travel", "see", "see_again", "story_here", "show", "ride", "climb", "back", "bare", "bare_up", "pool", "pool_home", "dunes", "dunes_home", "middle", "hill", "burrows", "burrows_home", "new_beach", "berg", "ice", "gap", "below", "bath", "pool_again", "boathouse", "old_house", "hut", "boathouse_in", "old_house_in", "hut_in", "bath_in", "below_in", "cupboard", "full", "full_up", "put_down", "take_along", "terrace", "more_shell", "shell_walk"],
	"find": ["gather", "gather_in", "ice_in", "kin_find", "wanted", "extra", "more", "beach", "ring", "fern", "tide", "tide_home", "lump", "lump_home", "stones", "frogs", "lamps", "vanes", "prints", "washing", "socks", "flag", "listen", "wind", "plug", "hook", "doorstep", "one_seed", "one_more", "kin_stuff", "hope_lost"],
	"meet": ["bartle", "lamp", "ines", "olive", "stone", "nell", "boat", "jetty", "friends", "postcard", "hope_favour", "hope_tell", "kin_meet"],
	"make": ["make", "make_for", "pattern", "basket", "wool", "sew", "unpack", "build", "room", "dresser", "kin_wheel", "kin_bowl", "kin_put", "kin_down", "kin_nest", "young_put", "young_nest", "young_wheel", "young_back", "kin_inside", "kin_wheel_in", "house_back", "sock_line", "crab_corner", "hope_begin", "hope_build", "hope_stage", "hope_make", "hope_craft", "bench", "lump_clean", "lump_mend", "lump_inside", "lump_bench", "hope_knit", "hope_knit_it", "pack", "rack"],
	"grow": ["plant", "pick", "water", "water_some", "garden", "beds", "beds_back", "field", "cross"],
	"cook": ["cook", "cook_new", "eat"],
	"crab": ["line_new", "line_late", "line_rest", "give", "shell", "big_shell", "book"],
	"try": ["look", "sky", "wear", "lift", "dig", "earth", "sock", "sock_inside", "pair", "cup", "rest", "choose", "creek", "crust", "new_shell"],
	"animal": ["kin_water", "kin_food", "kin_stroke", "young_warm"],
	"wait": ["wait"],
}


## The kind, or "" for an idea nobody has given one.
static func known(id: String) -> String:
	for kind: String in OF:
		if id in OF[kind]:
			return kind
	if id.begins_with(StoryJobs.IDEA):
		return StoryJobs.by_id(id.trim_prefix(StoryJobs.IDEA)).get("kind", "try")
	if id.begins_with(Story.STEP):
		return "meet" if Story.with_whom(Story.step_of(id)) != "" else "find"
	if Guide.MET_AT.has(id):
		return "animal"
	if id.begins_with("hope_"):  # Any other is a crab to meet.
		return "crab"
	return "try" if id.begins_with("use_") else ""


static func of(idea: Dictionary) -> String:
	var kind := known(idea.get("id", ""))
	if kind != "":
		return kind
	return {"satchel": "make", "beach": "go", "face": "go", "crab": "go", "pickup": "find", "secret": "find", "path": "go", "shell": "crab",
		"bartle": "meet", "nell": "meet", "ines": "meet", "olive": "meet"}.get(idea.get("at", ""), "try")
