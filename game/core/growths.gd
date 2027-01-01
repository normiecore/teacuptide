class_name Growths
extends RefCounted
## The six times that the giant crab grows, one for each part of the story, in order. What was the old crust (core/old_crust.gd),
## a ledge (core/ledge.gd) and the larger shell (core/moving.gd) stays just that. This says when each may come and what it is.
##
## A part that is over brings its growth, or a moment late in it ("grows" in data/story.json), and nothing else does: not
## how many beaches were seen, how full the garden is or what day it is. No ground costs anything. One at a time: the next waits until the one before is garden.
##
## Nothing is kept for it. Which have come is worked out from the ground there is, so a home that had more before it ever had
## a story keeps all of it, and only gets what it lacks. All of it is off with the story (core/story.gd).

enum {CRUST, LEDGE, SIDE, SLOPE, SHELL, TOP}

const SUMMIT := "terrace_9"  ## The highest ground of the second shell. It stays under crust until the last part is over.
const BY_SIDE := [LEDGE, SIDE, SLOPE]  ## Those that are a new side of the first shell, in order.
const TOLD := "growth_"  ## In front of its number, in the steps that have been seen: somebody has been told that it is there to be had.
const FRESH := 86400.0  ## Seconds that new ground is still news to whoever lives on it.


static func on() -> bool:
	return Story.on


## Whether this home has had it.
static func has_come(sim: Sim, n: int) -> bool:
	var open: Array = Rooms.garden(sim).terraces
	match n:
		CRUST: return OldCrust.FIRST.all(func(id: String) -> bool: return id in open)
		LEDGE, SIDE, SLOPE: return has_come(sim, SHELL) or Ledge.nth(sim) > BY_SIDE.find(n)
		SHELL: return Shell.is_second(sim.state)
		TOP: return SUMMIT in open
	return false


## How many new sides the first shell may have by now. Whoever never moves into another shell gets the last two once the
## story is over, so that nobody ends with less ground for having stayed.
static func sides(sim: Sim) -> int:
	if Story.has_ended(sim, TOP):
		return Grown.GROUND.size()
	return BY_SIDE.filter(func(n: int) -> bool: return is_ready(sim, n)).size()


## Whether the story has brought it: its part is over, or has come to the place where data/story.json says that it "grows".
static func is_ready(sim: Sim, n: int) -> bool:
	if Story.has_ended(sim, n):
		return true
	var early: Array = Story.about(n).get("grows", [])
	return not early.is_empty() and Story.part(sim) == n and Deeds.met(sim, early)


## The ground that came with it, or "". A home that had its sides before it had a story has one for each all the same, so
## what the story asks to be done there can be done in every home.
static func ground_of(sim: Sim, n: int) -> String:
	var open: Array = Rooms.garden(sim).terraces
	match n:
		CRUST: return OldCrust.FIRST[0] if has_come(sim, n) else ""
		LEDGE, SIDE, SLOPE:
			var sides := open.filter(func(id: String) -> bool: return id in Grown.GROUND)
			return sides[BY_SIDE.find(n)] if sides.size() > BY_SIDE.find(n) else ""
		TOP: return SUMMIT if SUMMIT in open else ""
	return ""


## Whether a square of the garden lies on it.
static func lies_on(sim: Sim, tile: Vector2i, n: int) -> bool:
	var id := ground_of(sim, n)
	return id != "" and Content.rect_of(id).has_point(tile)


## Which growth the next new side is. Past the third they are as the first was.
static func of_side(sim: Sim) -> int:
	var n := Ledge.nth(sim)
	return BY_SIDE[n] if n < BY_SIDE.size() else LEDGE


## Whether there is a new side to come now, with everything before it done.
static func is_side_due(sim: Sim) -> bool:
	return on() and not Shell.is_second(sim.state) and OldCrust.next(sim) == "" and Ledge.at(sim.state) == "" and not Ledge.is_budding(sim.state) and Ledge.nth(sim) < sides(sim)


## The ground whose crust is loose now, or "".
static func loose(sim: Sim) -> String:
	var id := OldCrust.next(sim) if on() else ""
	return id if OldCrust.is_loose(sim, id) else ""


## The part that has to be over before there is any more ground: what the next piece waits for, or -1 if nothing is waited for.
static func waits_for(sim: Sim) -> int:
	if not on() or loose(sim) != "" or is_side_due(sim) or Ledge.at(sim.state) != "" or Ledge.is_budding(sim.state):
		return -1
	if OldCrust.next(sim) != "":
		return TOP if OldCrust.next(sim) == SUMMIT else CRUST
	if Shell.is_second(sim.state) or Ledge.nth(sim) >= Grown.GROUND.size():
		return -1
	return BY_SIDE[Ledge.nth(sim)] if Ledge.nth(sim) < BY_SIDE.size() else TOP


## The ground that came last and is still news, or "". Animals and small crabs go and look at it.
static func newest(sim: Sim, now: float) -> String:
	if not on():
		return ""
	var events: Array = sim.state.get("events", [])
	for i in range(events.size() - 1, maxi(-1, events.size() - 60), -1):
		if events[i].get("type") == "terrace":
			return events[i].id if now - float(events[i].t) < FRESH and events[i].id in Rooms.garden(sim).terraces else ""
	return ""
