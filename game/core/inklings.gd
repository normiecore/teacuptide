class_name Inklings
extends RefCounted
## Lines on an ordinary day that are said once in a home and well apart, whoever says them, so that nobody hears two in one
## sitting and takes them for news. In data/folk.json and data/neighbours.json a line is one of them if its "after" has
## {"inkling": id}, with "others" for how many of the others have to come first.
## What was said is kept among the steps seen, as inkling:<id>:<how much had been heard in all by then>.

const MARK := "inkling:"
const FIRST := 25  ## Parts of anybody's story before the first.
const APART := 26  ## Parts of anybody's story between two of them: about three hours of play.


static func may(sim: Sim, id: String, others := 0) -> bool:
	var marks: Array = sim.state.steps_seen.filter(func(s: String) -> bool: return s.begins_with(MARK))
	if marks.size() < others or marks.any(func(s: String) -> bool: return s.get_slice(":", 1) == id):
		return false
	var last: int = marks.reduce(func(most: int, s: String) -> int: return maxi(most, int(s.get_slice(":", 2))), FIRST - APART)
	return Named.heard_all(sim) >= last + APART


## `line` is out of the data, and may be any other.
static func heard(sim: Sim, line: Variant) -> void:
	if line is Dictionary:
		for want: Dictionary in line.get("after", []):
			if want.has("inkling"):
				sim.mark_seen("%s%s:%d" % [MARK, want.inkling, Named.heard_all(sim)])
