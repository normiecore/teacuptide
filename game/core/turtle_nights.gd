class_name TurtleNights
extends RefCounted
## The nights on which the old turtle comes up on Long Sand. About one in three, always the same ones for the same home, and
## any night on which she has something to say or has said it. On the morning after, her tracks are still there. Nothing here is saved.

const Cast := preload("res://world/neighbours/beside_4.gd")
const WHO := "agnes"
const ONE_IN := 3
const NOON := 43200.0


## Which night a time belongs to: from one noon to the next, so that midnight doesn't change it.
static func night_of(at: float) -> int:
	return floori((at + GameClock.zone() - NOON) / 86400.0)


static func is_hers(sim: Sim, night: int) -> bool:
	return posmod(hash([str(sim.state.save_id), night, "turtle"]), ONE_IN) == 0


## `now` is a time between dusk and dawn.
static func is_here(sim: Sim, now: float) -> bool:
	return Named.all().has(WHO) and (_came(sim, night_of(now)) or Named.is_met(sim, WHO) and not Named.ready(sim, WHO, now).is_empty() or Cast.wants(sim, WHO))


## Whether it is one of hers, or she has told something in it: she doesn't go because she has been heard.
static func _came(sim: Sim, night: int) -> bool:
	return is_hers(sim, night) or Named.of(sim).get(WHO, Named.NEW).told.values().any(func(at: float) -> bool: return night_of(at) == night)


## Until noon, when the sea has been over them.
static func has_tracks(sim: Sim, now: float) -> bool:
	if (sim.by_night or sim.by_dusk) and is_here(sim, now):
		return true
	var hour := fposmod(now + GameClock.zone(), 86400.0)
	return Named.all().has(WHO) and hour < NOON and _came(sim, night_of(now))
