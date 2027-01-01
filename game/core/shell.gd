class_name Shell
extends RefCounted
## Which shell the giant crab carries, how high each piece of ground on it lies, and what colours its bands are. It was
## found with the first. Later it moves into a larger one, once and for good, where every thing keeps its square. There the
## player raises and lowers the ground, piece by piece.
##
## Everything that asks how high something at home is asks here, by the home it is in: two can be drawn at once.
## Kept in state.shell as {"nth": 1 or 2, "moved_utc": when it moved or null, "paint": [broad band, narrow band, and
## the shell itself where that is no longer cream] or [] for the ones it came with, "steps": {terrace: how many steps up or down}}. Once it has moved also "old": {"paint", "terraces", "in": who lives there (core/lodgers.gd)},
## what the first one looked like when it was left (core/moving.gd).

const FIRST := {"terrace_1": 9.7, "terrace_2": 10.75, "terrace_3": 11.8, "terrace_4": 12.85, "terrace_5": 10.4, "terrace_6": 10.4, "terrace_7": 8.9, "terrace_8": 9.0}
const SECOND := {"terrace_1": 9.7, "terrace_2": 10.9, "terrace_3": 12.6, "terrace_4": 16.6, "terrace_5": 13.4, "terrace_6": 13.9, "terrace_7": 10.5, "terrace_8": 10.3, "terrace_9": 17.4, "terrace_10": 15.2}
const ELSEWHERE := 9.7  ## A floor inside a house.
const STOREY := 2.3  ## From a floor to the one above.
const STEP := 0.6  ## Metres that a piece of ground goes up or down at a time,
const MOST := 2  ## and how many times each way. shell_two.py in tools/kiln/sculpts knows how far that is.
const FIXED := "terrace_1"  ## The ladder, the eyes and the claw all need it where it is.
## Where steps are cut from one piece of ground to the next, as [a square on one, the square beside it on the other]. They
## show where there is something to climb.
const WAYS := [[Vector2i(5, 0), Vector2i(5, -1)], [Vector2i(3, -4), Vector2i(3, -5)], [Vector2i(-2, -8), Vector2i(-3, -8)],
	[Vector2i(-5, -10), Vector2i(-5, -11)], [Vector2i(-4, -13), Vector2i(-3, -13)], [Vector2i(8, -12), Vector2i(9, -12)], [Vector2i(0, -10), Vector2i(0, -11)],
	[Vector2i(8, -10), Vector2i(8, -11)], [Vector2i(10, -10), Vector2i(10, -11)], [Vector2i(10, -4), Vector2i(10, -5)], [Vector2i(-5, -4), Vector2i(-5, -5)]]
const PAINTS := {"russet": "b4513f", "sea": "4f8d8c", "deep": "245f86", "coral": "dc8274", "sun": "dfa445", "plum": "6d4c79"}
const ITSELF := 2  ## Where the colour of the shell itself stands in its paint, after the two bands.
const CREAM := Color("f6ead6")
const CAME_WITH := {1: ["russet", "sea"], 2: ["sea", "deep"]}


## A colour is one of PAINTS or a flower whose colour the home knows (Colours), which comes out softer here than on cloth. For the
## shell itself, `all_over`, it is softer again.
static func is_colour(id: Variant) -> bool:
	return id is String and (PAINTS.has(id) or Wardrobe.dyes().has(id))


static func colour(id: String, all_over := false) -> Color:
	var c := Color(PAINTS.get(id, PAINTS.russet))
	if Wardrobe.dyes().has(id):
		c = Color(Wardrobe.dyes()[id])
		c = c.lerp(Color(c.get_luminance(), c.get_luminance(), c.get_luminance()), 0.38).lerp(CREAM, 0.06)
	return c.lerp(CREAM, 0.30) if all_over else c


static func _is_paint(it: Variant) -> bool:
	return it is Array and it.size() in [2, 3] and it.all(is_colour)


static func ensure(sim: Sim) -> void:
	if not sim.state.get("shell") is Dictionary:
		sim.state.shell = fresh()


static func fresh() -> Dictionary:
	return {"nth": 1, "moved_utc": null, "paint": [], "steps": {}}


static func nth(state: Dictionary) -> int:
	var it: Variant = state.get("shell")
	return 2 if it is Dictionary and it.get("nth", 1) == 2 else 1


## Whether it has moved into the larger one.
static func is_second(state: Dictionary) -> bool:
	return nth(state) == 2


## How high a level lies, in metres above the sea: a terrace, the floor above one, or a room.
static func top(state: Dictionary, level: String) -> float:
	if level.begins_with("above_"):
		return top(state, level.trim_prefix("above_")) + STOREY
	if not is_second(state):
		return FIRST.get(level, ELSEWHERE)
	return SECOND.get(level, ELSEWHERE) + STEP * steps(state, level)


## How many steps up, or down below 0, a piece of ground has gone.
static func steps(state: Dictionary, level: String) -> int:
	return int(state.shell.steps.get(level, 0)) if is_second(state) and state.shell.get("steps") is Dictionary else 0


## Whether it can go this much further up (1) or down (-1).
static func can_step(state: Dictionary, level: String, by: int) -> bool:
	return is_second(state) and level != FIXED and level in state.home.terraces and SECOND.has(level) and absi(steps(state, level) + by) <= MOST


static func step(sim: Sim, level: String, by: int) -> bool:
	if not can_step(sim.state, level, by):
		return false
	var now := steps(sim.state, level) + by
	if now == 0:
		sim.state.shell.steps.erase(level)
	else:
		sim.state.shell.steps[level] = now
	sim.dirty = true
	return true


## The two colours of its bands, by name, and a third for the shell itself unless that is cream.
static func paint(state: Dictionary) -> Array:
	var it: Variant = state.get("shell")
	return it.paint if it is Dictionary and _is_paint(it.get("paint")) else CAME_WITH[nth(state)]


## What one part of it has now: a band, or ITSELF, which is "" while it is cream.
static func part(state: Dictionary, which: int) -> String:
	var now := paint(state)
	return now[which] if which < now.size() else ""


## `to` is a colour, or "" for the one that part came with.
static func set_paint(sim: Sim, which: int, to: String) -> bool:
	if which not in [0, 1, ITSELF] or to != "" and not is_colour(to):
		return false
	if to == "" and which != ITSELF:
		to = CAME_WITH[nth(sim.state)][which]
	if part(sim.state, which) == to:
		return false
	var now := paint(sim.state).duplicate()
	if which < now.size():
		now[which] = to
	else:
		now.append(to)
	if now.size() > ITSELF and now[ITSELF] == "":
		now.pop_back()
	sim.state.shell.paint = [] if now == CAME_WITH[nth(sim.state)] else now
	sim.dirty = true
	return true


## Whether it, or the one it left, has a colour that builds before version 11 don't know. They would paint it over.
static func is_dyed(state: Dictionary) -> bool:
	var it: Variant = state.get("shell")
	var was: Variant = it.get("old") if it is Dictionary else null
	return [it, was].any(func(s: Variant) -> bool: return s is Dictionary and _is_paint(s.get("paint")) and (s.paint.size() > 2 or not s.paint.all(func(c: String) -> bool: return PAINTS.has(c))))


## Every piece of ground there is on this shell once all of it is open.
static func ground(state: Dictionary) -> Array:
	return (SECOND if is_second(state) else FIRST).keys()


## Whether two squares beside each other have steps between them.
static func has_way(a: Vector2i, b: Vector2i) -> bool:
	return [a, b] in WAYS or [b, a] in WAYS


## What a picture or a plan of a home needs of it, or {} where it is as everybody's was at first.
static func for_picture(state: Dictionary) -> Dictionary:
	var out := tidy(state.get("shell"))
	out.erase("moved_utc")
	out.erase("old")
	return out if out.nth == 2 or not out.paint.is_empty() else {}


## What is wrong with it put right, and what isn't known left out. Used for saved homes, and for what comes from friends.
static func tidy(it: Variant) -> Dictionary:
	var out := fresh()
	if not it is Dictionary:
		return out
	if (it.get("nth") is int or it.get("nth") is float) and int(it.nth) == 2:
		out.nth = 2
	if it.get("moved_utc") is int or it.get("moved_utc") is float:
		out.moved_utc = maxf(0.0, float(it.moved_utc))
	if _is_paint(it.get("paint")):
		out.paint = it.paint.duplicate()
	if out.nth == 2:
		out.old = tidy_old(it.get("old"))
	if out.nth == 2 and it.get("steps") is Dictionary:
		for level: Variant in it.steps:
			var by: Variant = it.steps[level]
			if level is String and level != FIXED and SECOND.has(level) and (by is int or by is float) and int(by) != 0 and is_finite(by):
				out.steps[level] = clampi(int(by), -MOST, MOST)
	return out


## Its ground in the order it stands here, whichever was opened first, so that Mend finds nothing to put right.
static func tidy_old(it: Variant) -> Dictionary:
	var paint_: Variant = it.get("paint") if it is Dictionary else null
	var land: Variant = it.get("terraces") if it is Dictionary else null
	var lives: Variant = it.get("in") if it is Dictionary else null
	return {"paint": paint_.duplicate() if _is_paint(paint_) else CAME_WITH[1].duplicate(),
		"terraces": FIRST.keys().filter(func(id: String) -> bool: return id == FIXED or land is Array and id in land),
		"in": Lodgers.WHO.filter(func(who: String) -> bool: return lives is Array and who in lives)}


## What the first shell looked like when it was left on the beach.
static func old(state: Dictionary) -> Dictionary:
	return tidy_old(state.shell.get("old") if state.get("shell") is Dictionary else null)
