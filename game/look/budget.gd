class_name Budget
extends RefCounted
## Keeps what is drawn within what a phone can draw, however much somebody builds. It counts each picture. When there is
## too much in one, everything is drawn from its simpler copies a little sooner, which begins with what is furthest off and
## smallest, until it fits. When there is room again the detail comes back. A home within the limit never meets it.

const MOST := 250000  ## Triangles in one picture. The aim is 260,000, and the count is always a moment old.
const ROOM := 0.78  ## Below this part of it, detail comes back. Less than a step apart, it would go back and forth.
const STEPS := [1.0, 1.4, 2.0, 2.8, 4.0, 5.6, 8.0, 11.0, 16.0]  ## How far off, in dots of the picture, a shape may be.
const HOT := 0.8  ## A hot phone gets this part.
const PICTURES := 3  ## Pictures before the count shows what the last step did.
const CALM := 0.6  ## Seconds of room before detail comes back.

var at := 0
var _wait := 0
var _calm := 0.0


## Told once for each picture that was drawn: what it cost. Returns how far off a shape may be now.
func step(dt: float, triangles: int, hot := false) -> float:
	var most := MOST * (HOT if hot else 1.0)
	_wait -= 1
	_calm = _calm + dt if triangles < most * ROOM else 0.0
	if _wait > 0 or triangles <= 0:
		return STEPS[at]
	if triangles > most and at < STEPS.size() - 1:
		at = mini(at + (2 if triangles > most * 1.25 else 1), STEPS.size() - 1)
		_wait = PICTURES
	elif _calm > CALM and at > 0:
		at -= 1
		_wait = PICTURES
		_calm = 0.0
	return STEPS[at]
