class_name Budget
extends RefCounted
## Keeps what is drawn within what a phone can draw, however much somebody builds. It counts each picture. When there is
## too much in one, everything is drawn from its simpler copies a little sooner, which begins with what is furthest off and
## smallest, until it fits. When there is room again the detail comes back. A home within the limit never meets it.

const MOST := 250000  ## Triangles in one picture. The aim is 260,000, and the count is always a moment old.
const ROOM := 0.78  ## Below this part of it, detail comes back. Less than a step apart, it would go back and forth.
const STEPS := [1.0, 1.4, 2.0, 2.8, 4.0, 5.6, 8.0, 11.0, 16.0]  ## How far off, in dots of the picture, a shape may be.
const HOT := 0.8  ## A hot phone gets this part.
const PICTURES := 5  ## Pictures before the count shows what the last step did: the garden is put together again first (world/batch.gd).
const FAR_OVER := 1.25  ## Above this much of it there is no time to be gentle.
const SOONER := 1.2  ## How fast it goes there: things then change one after another, not all in one picture. 1 is about three times as rough in a second,
const LATER := 0.5  ## and the way back takes its time.
const CALM := 0.6  ## Seconds of room before detail comes back.

var at := 0  ## The step it is on its way to,
var now := 1.0  ## and how far it has come.
var waits := false  ## Some of the garden hasn't been put together again since the last step (world/batch.gd), so the count says too much.
var _wait := 0
var _calm := 0.0


## How far off a shape may be when it gets there.
func goal() -> float:
	return STEPS[at]


## Told once for each picture that was drawn: what it cost. Returns how far off a shape may be now.
func step(dt: float, triangles: int, hot := false) -> float:
	var most := MOST * (HOT if hot else 1.0)
	_wait -= 1
	_calm = _calm + dt if triangles < most * ROOM else 0.0
	if now != STEPS[at]:
		now = minf(now * exp(SOONER * minf(dt, 0.1)), STEPS[at]) if now < STEPS[at] else maxf(now * exp(-LATER * minf(dt, 0.1)), STEPS[at])
		_wait = PICTURES
		return now
	var hurry := triangles > most * FAR_OVER
	if waits and not hurry:
		_wait = PICTURES
	if _wait > 0 or triangles <= 0:
		return now
	if triangles > most and at < STEPS.size() - 1:
		at = mini(at + (2 if hurry else 1), STEPS.size() - 1)
		if hurry:
			now = STEPS[at]
		_wait = PICTURES
	elif _calm > CALM and at > 0:
		at -= 1
		_wait = PICTURES
		_calm = 0.0
	return now
