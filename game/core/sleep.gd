class_name Sleep
extends RefCounted
## Nights that were slept through in the game. Some parts of the story need time to pass, such as a leg that heals, and whoever
## doesn't want to wait for it lies down and gets up in the morning. For the story a night slept is a night, by day too. The
## garden, the animals and the clock go on in real time, so nothing is grown or missed by it.
## Saved in state.sleep as {n: how many in all, nights_utc: [when], the last KEPT}.

const KEPT := 40  ## More than any part of the story waits for.
const LONGEST := 12  ## Nights ahead in which somebody's next part is looked for.


static func ensure(sim: Sim) -> void:
	if not sim.state.has("sleep"):
		sim.state.sleep = {"n": 0, "nights_utc": []}


## How many were slept through between two times.
static func between(sim: Sim, from: float, to: float) -> int:
	return sim.state.get("sleep", {}).get("nights_utc", []).filter(func(at: float) -> bool: return at > from and at <= to).size()


## The night goes by, or several. In the morning everybody may have moved on and has something to say again, as after a landing.
static func through(sim: Sim, now: float, nights := 1) -> void:
	ensure(sim)
	var kept: Dictionary = sim.state.sleep
	for i in nights:
		kept.nights_utc.append(now)
	kept.nights_utc = kept.nights_utc.slice(-KEPT)
	kept.n = int(kept.n) + nights
	for item: Dictionary in Wardrobe.items(sim):  # Whoever got something knitted has had it on for those days too.
		if item.get("given_utc") != null:
			item.given_utc = float(item.given_utc) - nights * 86400.0
	Folk.landed(sim)
	Favours.landed(sim)
	sim.dirty = true


## What somebody's next part of the story still waits for, once everything else in it is so: {"nights": how many, "evening": whether it
## has to be evening as well}, or {} if they have something to tell now or it isn't time that is missing.
static func waits(sim: Sim, id: String, now: float) -> Dictionary:
	if not Named.is_met(sim, id) or not Named.ready(sim, id, now).is_empty():
		return {}
	for n in LONGEST + 1:
		if n > 0 and not Named.ready(sim, id, now + n * 86400.0).is_empty():
			return {"nights": n, "evening": false}
		if not Named.after_dark(sim, id, now + n * 86400.0).is_empty():
			return {"nights": n, "evening": true}
	return {}


## Whose part comes soonest: {"who", "nights", "evening"}, or {}. With nobody waiting for time there is nothing to sleep for.
static func soonest(sim: Sim, now: float) -> Dictionary:
	var out := {}
	for id: String in Named.all():
		var it := waits(sim, id, now)
		if not it.is_empty() and (out.is_empty() or it.nights * 2 + int(it.evening) < out.nights * 2 + int(out.evening)):
			out = it.merged({"who": id})
	return out


## The phone's clock went backwards.
static func shift(sim: Sim, by: float) -> void:
	var kept: Dictionary = sim.state.get("sleep", {})
	kept.nights_utc = kept.get("nights_utc", []).map(func(at: float) -> float: return at + by)


static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var kept: Dictionary = state.sleep
	if not Mend.is_number(kept.get("n")):
		said.append("sleep.n")
		kept.n = 0
	if not kept.get("nights_utc") is Array:
		said.append("sleep.nights_utc")
		kept.nights_utc = []
	elif not kept.nights_utc.all(Mend.is_number):
		said.append("sleep.nights_utc")
		kept.nights_utc = kept.nights_utc.filter(Mend.is_number)
