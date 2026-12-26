class_name Sayings
extends RefCounted
## Lines that are heard often, each in more than one version. The first is always the one in words.json; after that they
## take turns, and none comes back until the others have been said. The other versions are in data/sayings.json.
## Saved in state.sayings as {key: times said}.

const TOLD := "~ "  ## A line that begins with this tells about somebody. Any other is what they say themselves. See ui/bubble.gd.

static var _one_row: RegEx
static var _more: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sayings.json"))


static func all() -> Dictionary:
	return _more


## The next of the others, or `otherwise` if there are none. For lines whose usual words are said somewhere else.
static func turn(sim: Sim, key: String, otherwise := "") -> String:
	return _in_turn(sim, key, _more[key]) if _more.has(key) else otherwise


static func next(sim: Sim, key: String, first: String) -> String:
	if not _more.has(key):
		return first
	# How long a ride has left is only known where the usual line says it too.
	return _in_turn(sim, key, [first] + _more[key].filter(func(line: String) -> bool: return "{left}" not in line or "{left}" in first))


static func _in_turn(sim: Sim, key: String, lines: Array) -> String:
	var said: Dictionary = sim.state.get_or_add("sayings", {})
	var times := int(said.get(key, 0))
	said[key] = times + 1
	sim.dirty = true
	return lines[times % lines.size()]


## The same for one row: "1 row" and "1 more row", where the words were written for many.
static func rows(text: String) -> String:
	if _one_row == null:
		_one_row = RegEx.create_from_string("(?<![0-9])1 (more )?rows")
	return _one_row.sub(text, "1 $1row", true)


## The same with a capital in front, for the start of a sentence.
static func capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)
